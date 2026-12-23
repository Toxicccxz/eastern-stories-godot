class_name PortalDefinition
extends RefCounted

## A way from one zone to a spawn marker in another zone, on the same map or a
## different one. The maps follow from the zones. `set_mark` is a mark the room's
## valid_leave() gives whoever goes this way (eight7.c: me->set("八卦阵", 1)).
var _portal_id: StringName
var _source_map_id: StringName
var _source_zone_id: StringName
var _destination_map_id: StringName
var _destination_zone_id: StringName
var _destination_spawn_point_id: StringName
var _legacy_room_id: StringName
var _legacy_command: String
var _set_mark: String = ""
var _also_mark: String = ""
var _gives_up: bool = false

var portal_id: StringName:
	get:
		return _portal_id
var source_map_id: StringName:
	get:
		return _source_map_id
## The mark (CharacterState.marks) taking this way sets to 1; empty when none.
var set_mark: String:
	get:
		return _set_mark
## Native (势力线第三批 绝尘 A; DECISIONS「八卦阵与追风剑」): one more mark taking this way sets to 1, kept
## where `set_mark` is used up (走出了八卦阵 beside eight7.c's 八卦阵, which the stream's search takes); "" none.
var also_mark: String:
	get:
		return _also_mark
## Native (DECISIONS「箭头指走得通的路」): the 放弃 of one who cannot get out (the 桃林, the 洞穴, the 绝地, the 玄冰):
## it puts them down in 雪亭镇's inn, and no guide leads that way while there is another.
var gives_up: bool:
	get:
		return _gives_up
var source_zone_id: StringName:
	get:
		return _source_zone_id
var destination_map_id: StringName:
	get:
		return _destination_map_id
var destination_zone_id: StringName:
	get:
		return _destination_zone_id
var destination_spawn_point_id: StringName:
	get:
		return _destination_spawn_point_id
## The ES2 room whose exit or command this portal carries.
var legacy_room_id: StringName:
	get:
		return _legacy_room_id
## The ES2 command that used it, e.g. "east" or "climb pine".
var legacy_command: String:
	get:
		return _legacy_command


func _init(
	p_portal_id: StringName = &"",
	p_source_map_id: StringName = &"",
	p_source_zone_id: StringName = &"",
	p_destination_map_id: StringName = &"",
	p_destination_zone_id: StringName = &"",
	p_destination_spawn_point_id: StringName = &"",
	p_legacy_room_id: StringName = &"",
	p_legacy_command: String = "",
) -> void:
	_portal_id = p_portal_id
	_source_map_id = p_source_map_id
	_source_zone_id = p_source_zone_id
	_destination_map_id = p_destination_map_id
	_destination_zone_id = p_destination_zone_id
	_destination_spawn_point_id = p_destination_spawn_point_id
	_legacy_room_id = p_legacy_room_id
	_legacy_command = p_legacy_command


static func from_record(reader: ContentRecordReader) -> PortalDefinition:
	var definition: PortalDefinition = PortalDefinition.new(
		StringName(reader.required_text("id")),
		&"",
		StringName(reader.required_text("from_zone")),
		&"",
		StringName(reader.required_text("to_zone")),
		StringName(reader.required_text("to_spawn")),
		StringName(reader.required_text("legacy_room")),
		reader.required_text("legacy_command"),
	)
	definition._set_mark = reader.text("set_mark")
	definition._also_mark = reader.text("also_mark")
	definition._gives_up = reader.boolean("gives_up", false)
	if not definition._also_mark.is_empty() and definition._set_mark.is_empty():
		reader.fail("also_mark", "one more mark beside a set_mark")
	reader.finish()
	return definition


## Copy with the maps of its source and destination zones filled in.
func with_maps(source_map_id: StringName, destination_map_id: StringName) -> PortalDefinition:
	var copy := PortalDefinition.new(
		_portal_id,
		source_map_id,
		_source_zone_id,
		destination_map_id,
		_destination_zone_id,
		_destination_spawn_point_id,
		_legacy_room_id,
		_legacy_command,
	)
	copy._set_mark = _set_mark
	copy._also_mark = _also_mark
	copy._gives_up = _gives_up
	return copy


func is_valid() -> bool:
	return (
		not _portal_id.is_empty()
		and not _source_map_id.is_empty()
		and not _source_zone_id.is_empty()
		and not _destination_map_id.is_empty()
		and not _destination_zone_id.is_empty()
		and not _destination_spawn_point_id.is_empty()
		and not _legacy_room_id.is_empty()
		and not _legacy_command.is_empty()
	)
