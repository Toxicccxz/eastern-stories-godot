class_name WorldLandmarkDefinition
extends RefCounted

## Something in a zone the player can select, look at and use: an ES2 room
## item (`set("item_desc")`) with a verb such as `climb` or `hold`. Using it
## moves the player through one of its portals; the policy decides which.
## `portal` always takes the single portal; `vine` rolls dodge (epath2.c);
## `hidden_passage` does not move the player: each use is one push, and the
## `pushes`-th opens its two portals (the way down and the way back) for
## `open_seconds` (weapon_storage.c). One with a single portal opens only the way
## there, the way back being an ordinary exit, and one with `every_push` 1 has no count:
## every push opens it (d/village/road6.c's grass); `push` is said only when authored. One
## with `closes_on_time` 1 shuts when its time is up even on a player beyond it (d/chuenyu/
## tunnel4.c's slab; the native rule waits for them, DECISIONS 4C), who reads `close_beyond`
## there when authored. `bury` buries the `buried` item lying in the
## zone and rolls the player's kar: the `reward` item falls, or the player falls
## through its portal (cave5.c do_bury()). A `portal` landmark may say its LPC
## line (`use`, message_vision() to the mover) instead of the action's name. A
## `look` landmark is only looked at (a sign, a stone tablet): no action, no portal.
## `join_class` is std/room/class_guild.c's join, on the thing that tells of it (the
## 正厅's sign): a player with no class takes its `class` (`joined`); one with a class
## is refused (`refused`). `push_stone` (closed.c do_push()): below `force`, `max_force`
## or `force_factor` the push is `weak`; else it costs gin, kee and sen (`push`) and
## when random(`random`) is 0 the stone rolls away (`rolled`) and the player goes
## through its portal. `search` (water.c do_search()): `search`; with the `mark`,
## random(`random`) other than 0 gives the `reward` item (`found`, the mark stays),
## else the mark goes (`nothing` either way without it). `look_spawn` (house3.c
## call_spider()) is looked at: while fewer than `limit` came since the room's reset
## and its summoned `spawn` has a free point, a look calls one in (`spawn`). A `look`
## landmark may `teach` marks: what it tells the player now know (d/latemoon/latebook.c's
## picture names two dances). `take` (park/moonc.c do_pick(), latemoon2.c do_take("cloth"))
## gives the `reward` item while fewer than `limit` were taken since the room's reset
## (`take`); after that it says `empty`. A `take` landmark may have a `guard`: while an
## NPC of that definition is present() in the zone (standing or lying unconscious) it
## says `guarded` and gives nothing (d/sanyen/kitchen.c's cook). A `vine` may set `below`,
## the dodge draw that falls (5 when unset: epath2.c; d/choyin/guyehill.c 30), and needs no
## observer lines where nobody else hears the fall. `lift` (d/choyin/w_street1.c do_lift())
## counts each lift since the room's reset (`lift`); once that count and str / `divisor`
## reach `limit` it opens (`open`) and the player falls through its portal (`closed` there).
## `note_maze` (d/choyin/taolin.c) is the note whose line (`read`) names the way out of a
## room whose ways all lead back into it: one of its `notes`, drawn anew after each way taken.
## Its `enter` portal sets the character's `counter` to `steps`; each way taken (a passage of
## this map out of the zone, its legacy_command the way) is judged against the note: the way
## it names brings the way out `nearer` steps closer, any other `further` steps further, and
## the right way taken with no more than `nearer` left leads out (`out`, the counter gone,
## the `mark` given) through its one portal.
## `dial` (d/city/jitan.c's button) is a hidden passage worked by turns: each of its `turns` is
## an action of its own (`action`, the button) that counts one `count` and says its `line`;
## its own action (press) opens the way down here and the way up below for `open_seconds`
## (`open`) when the counts are its `combination` and the way is shut, and clears the counts
## (owner's M4, 默认: a press that opens nothing clears them too). The room's reset() clears
## them. A dial closes on time even on a player below (`close` here, `close_below` there):
## `dial_below` (owner Q2 (a)) is the thing below that `opens` the same way from there
## (`open_below`) for the same time.
## `find_way` (native, DECISIONS「老松林的林径与藏起来的寨门」) is the clue that finds a hidden
## way: its action gives the player its `mark` (`found`), and every door whose `found_by` is
## that mark opens and stays open, on Continue too; used again it only says `again`.
const POLICIES: Dictionary[StringName, Dictionary] = {
	&"portal": {"portals": 1, "messages": [], "optional_messages": ["use"], "settings": [], "items": []},
	&"vine": {"portals": 2, "messages": ["hold", "fall", "climb"], "optional_messages": ["fall_observer", "climb_observer"], "settings": [], "optional_settings": ["below"], "items": []},
	&"hidden_passage": {"portals": 1, "optional_portals": 1, "messages": ["open", "close"], "optional_messages": ["push", "close_beyond"], "settings": ["pushes", "open_seconds"], "optional_settings": ["every_push", "closes_on_time"], "items": []},
	&"bury": {"portals": 1, "messages": ["bury", "book", "paper", "fall"], "settings": [], "items": ["buried", "reward"], "optional_items": ["with"], "optional_mark": true},
	&"look": {"portals": 0, "messages": [], "settings": [], "items": [], "no_action": true},
	&"join_class": {"portals": 0, "messages": ["joined", "refused"], "settings": [], "items": [], "class": true},
	&"push_stone": {"portals": 1, "messages": ["weak", "push", "rolled"], "settings": ["force", "max_force", "force_factor", "gin", "kee", "sen", "random"], "items": []},
	&"search": {"portals": 0, "messages": ["search", "found", "nothing"], "settings": ["random"], "items": ["reward"], "mark": true},
	&"look_spawn": {"portals": 0, "messages": ["spawn"], "settings": ["limit"], "items": [], "no_action": true, "spawn": true},
	&"take": {"portals": 0, "messages": ["take", "empty"], "optional_messages": ["guarded"], "settings": ["limit"], "items": ["reward"]},
	&"lift": {"portals": 1, "messages": ["lift", "open", "closed"], "settings": ["limit", "divisor"], "items": []},
	&"note_maze": {"portals": 1, "messages": ["read", "out"], "settings": ["steps", "nearer", "further"], "items": [], "mark": true, "maze": true},
	&"dial": {"portals": 2, "messages": ["open", "close", "open_below", "close_below"], "settings": ["open_seconds"], "items": [], "turns": true},
	&"dial_below": {"portals": 0, "messages": [], "settings": [], "items": [], "opens": true},
	&"find_way": {"portals": 0, "messages": ["found", "again"], "settings": [], "items": [], "mark": true},
}
## The policies whose portals stay shut until the landmark opens them.
const HIDDEN_POLICIES: Array[StringName] = [&"hidden_passage", &"dial"]
## Every setting some policy names (an integer field of the record).
const SETTINGS: Array[String] = ["pushes", "open_seconds", "every_push", "closes_on_time", "force", "max_force", "force_factor", "gin", "kee", "sen", "random", "limit", "divisor", "below", "steps", "nearer", "further"]


## One of a dial's turns (jitan.c turn button forward): its button, what it counts and its line.
class Turn:
	extends RefCounted
	var action: String = ""
	var count: String = ""
	var line: String = ""


## One of a landmark's `looks`: its text for one bearing every one of its marks, while its
## `happening` ("<map>/<id>", a RoadHappeningTable's; "" none asked) is under way.
class Look:
	var marks: Array[String] = []
	var happening: String = ""
	var long: String = ""

	## {marks?, happening?, long}: one of the two at least.
	static func read(record: ContentRecordReader) -> Look:
		var look := Look.new()
		look.marks = record.text_list("marks")
		look.happening = record.text("happening")
		look.long = record.required_text("long")
		record.finish()
		if look.marks.is_empty() and look.happening.is_empty():
			record.fail("marks", "a look is for one bearing marks, or for a road happening under way")
		return look

	func shows(p_marks: Dictionary[String, int], roads: Dictionary[String, int]) -> bool:
		if not happening.is_empty() and int(roads.get(happening, 0)) <= 0:
			return false
		return marks.all(func(mark: String) -> bool: return p_marks.get(mark, 0) != 0)


## One of a note_maze's notes: what it reads and the way it names (a portal's legacy_command).
class MazeNote:
	extends RefCounted
	var text: String = ""
	var way: StringName = &""

var _landmark_id: StringName
var _map_id: StringName
var _zone_id: StringName
var _display_name: String
var _description: String
var _action_label: String
var _policy: StringName
var _portal_ids: Array[StringName] = []
var _requires_contact: bool
var _messages: Dictionary[String, String] = {}
var _settings: Dictionary[String, int] = {}
var _items: Dictionary[String, StringName] = {}
var _class_id: StringName = &""
var _mark: String = ""
var _spawn_id: StringName = &""
var _teaches: Array[String] = []
var _guard_npc_id: StringName = &""
var _notes: Array[MazeNote] = []
var _counter: String = ""
var _enter_portal_id: StringName = &""
var _turns: Array[Turn] = []
var _combination: Dictionary[String, int] = {}
var _opens: StringName = &""
## Native (势力线第三批 绝尘 A; DECISIONS「八卦阵与追风剑」): a search's `once_mark`: what it finds goes to the
## player once — the find marks them, and one so marked finds nothing again; "" (ES2) finds while the mark holds.
var _once_mark: String = ""
var _legacy_source_path: String
## Native (第八章 A): `looks` [{marks, long}]: what one bearing all those marks sees instead of
## `long` (the first that fits; the 封坛 after the sword is drawn, the 刻字 to one who read the 铜牒).
var _looks: Array[Look] = []

var landmark_id: StringName:
	get:
		return _landmark_id
var map_id: StringName:
	get:
		return _map_id
var zone_id: StringName:
	get:
		return _zone_id
var display_name: String:
	get:
		return _display_name
var description: String:
	get:
		return _description
var action_label: String:
	get:
		return _action_label
var policy: StringName:
	get:
		return _policy
## The first portal; the only one for the `portal` policy.
var portal_id: StringName:
	get:
		return &"" if _portal_ids.is_empty() else _portal_ids[0]
## The player must stand inside the landmark's scene area, not only in its zone.
var requires_contact: bool:
	get:
		return _requires_contact
var legacy_source_path: String:
	get:
		return _legacy_source_path
## The class a `join_class` landmark gives (fighter).
var class_id: StringName:
	get:
		return _class_id
## The mark a `search` landmark needs (CharacterState.marks).
var mark: String:
	get:
		return _mark
## A search's mark of what it already gave (`once_mark`); "" none.
var once_mark: String:
	get:
		return _once_mark
## The summoned spawn a `look_spawn` landmark calls in.
var spawn_id: StringName:
	get:
		return _spawn_id
## The marks a `look` landmark gives whoever looks at it.
var teaches: Array[String]:
	get:
		return _teaches.duplicate()
## The NPC whose presence keeps a `take` landmark from giving (kitchen.c's cook).
var guard_npc_id: StringName:
	get:
		return _guard_npc_id
## A note_maze's notes, in authored order.
var notes: Array[MazeNote]:
	get:
		return _notes.duplicate()
## The CharacterState.counters name a note_maze counts its steps in (taolin_steps).
var counter: String:
	get:
		return _counter
## The portal into a note_maze's zone that sets its counter (entrance.c east).
var enter_portal_id: StringName:
	get:
		return _enter_portal_id
## A dial's turns, in authored order (each an action of its own).
var turns: Array[Turn]:
	get:
		return _turns.duplicate()
## The counts a dial's press asks for (forward 1, backward 3).
var combination: Dictionary[String, int]:
	get:
		return _combination.duplicate()
## The dial a dial_below landmark opens from below.
var opens: StringName:
	get:
		return _opens
## Whether its portals stay shut until it opens them (hidden_passage, dial).
var is_hidden_passage: bool:
	get:
		return HIDDEN_POLICIES.has(_policy)


func _init(
	p_landmark_id: StringName = &"",
	p_zone_id: StringName = &"",
	p_display_name: String = "",
	p_description: String = "",
	p_action_label: String = "",
	p_policy: StringName = &"portal",
	p_portal_ids: Array[StringName] = [],
	p_requires_contact: bool = false,
	p_messages: Dictionary[String, String] = {},
	p_legacy_source_path: String = "",
	p_map_id: StringName = &"",
) -> void:
	_landmark_id = p_landmark_id
	_zone_id = p_zone_id
	_display_name = p_display_name
	_description = p_description
	_action_label = p_action_label
	_policy = p_policy
	_portal_ids = p_portal_ids.duplicate()
	_requires_contact = p_requires_contact
	_messages = p_messages.duplicate()
	_legacy_source_path = p_legacy_source_path
	_map_id = p_map_id


static func from_record(reader: ContentRecordReader) -> WorldLandmarkDefinition:
	var portal_ids: Array[StringName] = []
	for id: String in reader.text_list("portals"):
		portal_ids.append(StringName(id))
	var messages: Dictionary[String, String] = {}
	var message_reader: ContentRecordReader = reader.child("messages")
	if message_reader != null:
		for key: String in message_reader.keys():
			messages[key] = message_reader.required_text(key)
		message_reader.finish()
	var settings: Dictionary[String, int] = {}
	for key: String in SETTINGS:
		if reader.has(key):
			settings[key] = reader.required_integer(key)
	var definition: WorldLandmarkDefinition = WorldLandmarkDefinition.new(
		StringName(reader.required_text("id")),
		StringName(reader.required_text("zone")),
		reader.required_text("name"),
		reader.required_text("long"),
		reader.text("action") if POLICIES.get(StringName(reader.text("policy", "portal")), {}).get("no_action", false) else reader.required_text("action"),
		StringName(reader.text("policy", "portal")),
		portal_ids,
		reader.boolean("contact", false),
		messages,
		reader.required_text("legacy_source"),
	)
	definition._settings = settings
	definition._class_id = StringName(reader.text("class"))
	definition._mark = reader.text("mark")
	definition._spawn_id = StringName(reader.text("spawn"))
	definition._teaches = reader.text_list("teaches")
	definition._guard_npc_id = StringName(reader.text("guard"))
	for record: ContentRecordReader in reader.children("notes"):
		var note := MazeNote.new()
		note.text = record.required_text("text")
		note.way = StringName(record.required_text("way"))
		record.finish()
		definition._notes.append(note)
	definition._counter = reader.text("counter")
	definition._enter_portal_id = StringName(reader.text("enter"))
	for record: ContentRecordReader in reader.children("turns"):
		var turn := Turn.new()
		turn.action = record.required_text("action")
		turn.count = record.required_text("count")
		turn.line = record.required_text("line")
		record.finish()
		definition._turns.append(turn)
	definition._combination = reader.integer_map("combination")
	definition._opens = StringName(reader.text("opens"))
	definition._once_mark = reader.text("once_mark")
	for record: ContentRecordReader in reader.children("looks"):
		definition._looks.append(Look.read(record))
	var item_reader: ContentRecordReader = reader.child("items")
	if item_reader != null:
		for key: String in item_reader.keys():
			definition._items[key] = StringName(item_reader.required_text(key))
		item_reader.finish()
	reader.finish()
	if not POLICIES.has(definition.policy):
		reader.fail("policy", "unsupported landmark policy '%s'" % definition.policy)
		return definition
	var rule: Dictionary = POLICIES[definition.policy]
	if rule.get("no_action", false) and not definition.action_label.is_empty():
		reader.fail("action", "a '%s' landmark is only looked at" % definition.policy)
	if definition.class_id.is_empty() == bool(rule.get("class", false)):
		reader.fail("class", "only a join_class landmark names a class, and it must")
	if definition.mark.is_empty() == bool(rule.get("mark", false)) and not rule.get("optional_mark", false):
		reader.fail("mark", "only a search, note_maze, find_way or bury landmark names a mark, and the first three must")
	if not definition._once_mark.is_empty() and definition.policy != &"search":
		reader.fail("once_mark", "only a search finds once")
	var maze: bool = rule.get("maze", false)
	if definition._notes.is_empty() == maze or definition._counter.is_empty() == maze or definition._enter_portal_id.is_empty() == maze:
		reader.fail("notes", "only a note_maze landmark has notes, a counter and an enter portal, and it must")
	if definition.spawn_id.is_empty() == bool(rule.get("spawn", false)):
		reader.fail("spawn", "only a look_spawn landmark names a spawn, and it must")
	if not definition._teaches.is_empty() and definition.policy not in [&"look", &"bury"]:
		reader.fail("teaches", "only a look or bury landmark teaches marks")
	var dial: bool = rule.get("turns", false)
	if definition._turns.is_empty() == dial or definition._combination.is_empty() == dial:
		reader.fail("turns", "only a dial has turns and a combination, and it must")
	var counted: Array[String] = []
	for turn: Turn in definition._turns:
		if counted.has(turn.count) or turn.action == definition.action_label:
			reader.fail("turns", "each turn counts its own count and has its own action")
		counted.append(turn.count)
	for count: String in definition._combination:
		if not counted.has(count) or definition._combination[count] < 0:
			reader.fail("combination", "'%s' is no turn's count" % count)
	if definition._opens.is_empty() == bool(rule.get("opens", false)):
		reader.fail("opens", "only a dial_below opens a dial, and it must")
	if not definition._guard_npc_id.is_empty() and definition.policy != &"take":
		reader.fail("guard", "only a take landmark has a guard")
	if definition._guard_npc_id.is_empty() == messages.has("guarded") and definition.policy == &"take":
		reader.fail("messages", "a guard says `guarded`, and only a guard")
	if portal_ids.size() < int(rule["portals"]) or portal_ids.size() > int(rule["portals"]) + int(rule.get("optional_portals", 0)):
		reader.fail("portals", "policy '%s' needs %d portal(s)" % [definition.policy, rule["portals"]])
	var keys: Array = messages.keys()
	for optional: String in rule.get("optional_messages", []):
		keys.erase(optional)
	keys.sort()
	var expected: Array = (rule["messages"] as Array).duplicate()
	expected.sort()
	if keys != expected:
		reader.fail("messages", "policy '%s' needs exactly %s" % [definition.policy, expected])
	var item_keys: Array = definition._items.keys()
	for optional: String in rule.get("optional_items", []):
		item_keys.erase(optional)
	item_keys.sort()
	var expected_items: Array = (rule["items"] as Array).duplicate()
	expected_items.sort()
	if item_keys != expected_items:
		reader.fail("items", "policy '%s' needs exactly the items %s" % [definition.policy, expected_items])
	var setting_keys: Array = settings.keys()
	for optional: String in rule.get("optional_settings", []):
		setting_keys.erase(optional)
	setting_keys.sort()
	var expected_settings: Array = (rule["settings"] as Array).duplicate()
	expected_settings.sort()
	if setting_keys != expected_settings:
		reader.fail("", "policy '%s' needs exactly the settings %s" % [definition.policy, expected_settings])
	for key: String in settings:
		if settings[key] < 1:
			reader.fail(key, "must be at least 1")
	return definition


## Copy placed on the map of its zone.
func with_map(map_id: StringName) -> WorldLandmarkDefinition:
	var copy: WorldLandmarkDefinition = WorldLandmarkDefinition.new(_landmark_id, _zone_id, _display_name, _description, _action_label, _policy, _portal_ids, _requires_contact, _messages, _legacy_source_path, map_id)
	copy._items = _items.duplicate()
	copy._settings = _settings.duplicate()
	copy._class_id = _class_id
	copy._mark = _mark
	copy._spawn_id = _spawn_id
	copy._teaches = _teaches.duplicate()
	copy._guard_npc_id = _guard_npc_id
	copy._notes = _notes.duplicate()
	copy._counter = _counter
	copy._enter_portal_id = _enter_portal_id
	copy._turns = _turns.duplicate()
	copy._combination = _combination.duplicate()
	copy._opens = _opens
	copy._once_mark = _once_mark
	copy._looks = _looks.duplicate()
	return copy


## What one bearing `marks` sees: the first of `looks` whose marks they all bear (and whose road
## happening is under way in `roads`, CharacterState.roads), else `long`.
func description_for(marks: Dictionary[String, int], roads: Dictionary[String, int] = {}) -> String:
	for look: Look in _looks:
		if look.shows(marks, roads):
			return look.long
	return _description


func looks() -> Array[Look]:
	return _looks.duplicate()


func portal_ids() -> Array[StringName]:
	return _portal_ids.duplicate()


## Authored ES2 text the policy prints, by key (see POLICIES).
func message(key: String) -> String:
	return _messages.get(key, "")


## A policy's authored number (see POLICIES), e.g. `pushes`; 0 when absent.
func setting(key: String) -> int:
	return _settings.get(key, 0)


## taolin.c do_go(): whether taking a way with `steps` left leads out (the note's way, no
## more than `nearer` left).
func leads_out(steps: int, right: bool) -> bool:
	return right and steps <= setting("nearer")


## The steps left after a way that does not lead out: `nearer` fewer for the note's way,
## `further` more for any other.
func steps_after(steps: int, right: bool) -> int:
	return steps - setting("nearer") if right else steps + setting("further")


## A policy's item by role (see POLICIES), e.g. `reward`; empty when absent.
func item(key: String) -> StringName:
	return _items.get(key, &"")


func is_valid() -> bool:
	return (
		not _landmark_id.is_empty()
		and not _zone_id.is_empty()
		and not _display_name.is_empty()
		and not _description.is_empty()
		and POLICIES.has(_policy)
		and _action_label.is_empty() == bool(POLICIES[_policy].get("no_action", false))
		and _portal_ids.size() >= int(POLICIES[_policy]["portals"])
		and _portal_ids.size() <= int(POLICIES[_policy]["portals"]) + int(POLICIES[_policy].get("optional_portals", 0))
		and not _legacy_source_path.is_empty()
	)
